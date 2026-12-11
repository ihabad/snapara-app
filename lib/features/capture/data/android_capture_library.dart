import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../../private_storage/data/android_private_storage_probe.dart';
import '../../private_storage/domain/private_storage.dart';
import '../domain/capture_media.dart';

/// Every operation is scoped to a synthetic native vault lease.
final class AndroidCaptureLibrary implements NativeMediaLibrary {
  AndroidCaptureLibrary(this._store, this._identity);

  final AndroidPrivateStorageProbe _store;
  final StorageIdentity _identity;
  static const _native = MethodChannel('app.snapara/native_media');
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
        final response = await switch (request.photo) {
          SamplePhoto photo => _store.importCaptureFixture(
            slot: photo.slot,
            journey: request.journey,
            takenAt: request.takenAt,
            pose: request.pose.name,
          ),
          NativePhoto photo => _store.saveStagedPhoto(
            id: photo.ticket,
            journey: request.journey,
            takenAt: request.takenAt,
            pose: request.pose.name,
          ),
          UnavailablePick() => throw const StorageException(
            StorageFailure.invalidMedia,
          ),
        };
        final saved = _parse(response);
        final photo = request.photo;
        if (photo is NativePhoto &&
            photo.sha256 != null &&
            photo.sha256 != saved.sha256) {
          throw const StorageException(StorageFailure.integrity);
        }
        return saved;
      });

  Future<void> prepare() => _withSession(() async {});

  Future<NativePhoto> reviewNative(String ticket, {String? sha256}) =>
      _withSession(() async {
        final preview = await _store.readStagedPhoto(ticket);
        final codec = await ui.instantiateImageCodec(preview);
        try {
          final frame = await codec.getNextFrame();
          try {
            return NativePhoto(
              ticket: ticket,
              preview: preview,
              width: frame.image.width,
              height: frame.image.height,
              sha256: sha256,
            );
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      });

  @override
  Future<List<CaptureInput>> pickPhotos() async {
    await prepare();
    final tokens = await _native.invokeListMethod<String>('pickPhotos') ?? [];
    if (tokens.isEmpty) return [];
    // Android may pause its Activity without sending Flutter a hidden state
    // while the system picker is shown. Renew the native vault lease either way.
    await close();
    final photos = <CaptureInput>[];
    for (final (index, token) in tokens.indexed) {
      String? ticket;
      try {
        final staged = await _withSession(() => _store.stagePickedPhoto(token));
        ticket = staged;
        photos.add(await reviewNative(staged));
      } catch (_) {
        if (ticket != null) {
          try {
            await _withSession(() => _store.discardStagedPhoto(ticket!));
          } catch (_) {
            // A revoked session clears pending buffers on the native side.
          }
        }
        photos.add(UnavailablePick(index));
      }
    }
    return photos;
  }

  @override
  Future<void> discard(NativePhoto photo) async {
    if (_opening != null) {
      await _store.discardStagedPhoto(photo.ticket);
    }
  }

  @override
  Future<Uint8List> archiveThumbnail(String original) =>
      _withSession(() => _store.readArchiveThumbnail(original));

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
