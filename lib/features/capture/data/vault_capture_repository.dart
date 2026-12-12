import 'dart:async';

import 'package:flutter/services.dart';

import '../../private_storage/data/android_private_vault.dart';
import '../../private_storage/domain/private_storage.dart';
import '../domain/alignment.dart';
import '../domain/capture_media.dart';

final class TrashedPhoto {
  const TrashedPhoto({
    required this.photo,
    required this.removedAt,
    required this.purgeAt,
    required this.restorable,
  });

  final CapturedPhoto photo;
  final DateTime removedAt;
  final DateTime purgeAt;
  final bool restorable;

  int daysRemainingAt(DateTime now) {
    final diff = purgeAt.difference(now);
    if (diff.isNegative) return 0;
    return diff.inDays + (diff.inHours % 24 > 0 ? 1 : 0);
  }
}

abstract interface class ProductionCaptureRepository
    implements NativeMediaLibrary {
  Future<CapturedPhoto> saveCaptured({
    required NativePhoto photo,
    required String journeyId,
    required CapturePose pose,
    required DateTime takenAt,
    PhotoAlignment? alignment,
  });

  Future<List<CapturedPhoto>> listCaptures({
    String? journeyId,
    CapturePose? pose,
    int offset = 0,
    int limit = 16,
  });

  Future<Uint8List> readOriginal(String id);

  Future<void> moveToRecentlyDeleted(String id, DateTime removedAt);

  Future<List<TrashedPhoto>> listRecentlyDeleted({
    String? journeyId,
    required DateTime now,
  });

  Future<void> restoreFromRecentlyDeleted(String id, DateTime now);

  Future<void> permanentlyDeletePhoto(String id);

  Future<int> purgeExpired(DateTime now);
}

final class ProductionCameraDriver implements DeviceCaptureDriver {
  ProductionCameraDriver({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel('app.snapara/vault_media') {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'cameraInterrupted') {
        _texture = null;
        _interruptions.add(null);
      }
    });
  }

  final MethodChannel _channel;
  final _interruptions = StreamController<void>.broadcast();
  CaptureTexture? _texture;
  int _generation = 0;

  @override
  CaptureTexture? get texture => _texture;

  @override
  Stream<void> get interruptions => _interruptions.stream;

  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) async {
    final generation = ++_generation;
    _texture = null;
    try {
      final code = await _channel.invokeMethod<String>(
        requestAccess ? 'requestPermission' : 'permission',
      );
      if (generation != _generation) return CameraAccess.unavailable;
      final state = CameraAccess.values.asNameMap()[code];
      if (state != CameraAccess.ready) return state ?? CameraAccess.unavailable;
      final data = await _channel.invokeMapMethod<String, Object>(
        'openCamera',
        {'front': facing == CameraFacing.front},
      );
      if (data == null || generation != _generation) {
        return CameraAccess.unavailable;
      }
      final id = data['id'];
      final width = data['width'];
      final height = data['height'];
      final rotation = data['rotation'];
      final mirror = data['mirror'];
      if (id is! num ||
          width is! num ||
          height is! num ||
          rotation is! num ||
          mirror is! bool) {
        return CameraAccess.unavailable;
      }
      _texture = (
        id: id.toInt(),
        width: width.toInt(),
        height: height.toInt(),
        quarterTurns: rotation.toInt() ~/ 90,
        mirror: mirror,
      );
      return CameraAccess.ready;
    } on MissingPluginException {
      return CameraAccess.unavailable;
    } on PlatformException {
      return CameraAccess.unavailable;
    }
  }

  @override
  Future<NativePhoto> capture(CameraFacing facing) async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('takePhoto');
      if (raw == null) {
        throw const StorageException(StorageFailure.unavailable);
      }
      return parseStagedNativePhoto(raw);
    } on MissingPluginException {
      throw const StorageException(StorageFailure.unavailable);
    } on PlatformException {
      throw const StorageException(StorageFailure.unavailable);
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await _channel.invokeMethod<void>('openSettings');
    } on MissingPluginException {
      // Ignore on unsupported hosts.
    } on PlatformException {
      // Ignore on unsupported hosts.
    }
  }

  @override
  Future<void> close() async {
    ++_generation;
    _texture = null;
    try {
      await _channel.invokeMethod<void>('closeCamera');
    } on MissingPluginException {
      // Ignore on unsupported hosts.
    } on PlatformException {
      // Safe best-effort shutdown.
    }
  }

  static NativePhoto parseStagedNativePhoto(Map<Object?, Object?> raw) {
    final ticket = raw['ticket'];
    final preview = raw['preview'];
    final width = raw['width'];
    final height = raw['height'];
    if (ticket is! String ||
        preview is! Uint8List ||
        width is! num ||
        height is! num) {
      throw const StorageException(StorageFailure.unavailable);
    }
    final suggestedMs = (raw['suggestedTakenAtMs'] as num?)?.toInt();
    return NativePhoto(
      ticket: ticket,
      path: raw['path'] as String?,
      preview: preview,
      width: width.toInt(),
      height: height.toInt(),
      sha256: raw['sha256'] as String?,
      exifDate: raw['exifDate'] as String?,
      suggestedTakenAt: suggestedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(suggestedMs, isUtc: true),
      orientation: (raw['orientation'] as num?)?.toInt(),
    );
  }
}

final class VaultCaptureRepository implements ProductionCaptureRepository {
  VaultCaptureRepository(
    this._catalog, {
    MethodChannel? mediaChannel,
  }) : _media = mediaChannel ?? const MethodChannel('app.snapara/vault_media');

  final PrivateCatalogGateway _catalog;
  final MethodChannel _media;

  @override
  Future<CapturedPhoto> saveSample(CaptureRequest request) async {
    final photo = request.photo;
    if (photo is! NativePhoto) {
      throw const StorageException(StorageFailure.invalidMedia);
    }
    return saveCaptured(
      photo: photo,
      journeyId: request.journey,
      pose: request.pose,
      takenAt: request.takenAt,
    );
  }

  @override
  Future<CapturedPhoto> saveCaptured({
    required NativePhoto photo,
    required String journeyId,
    required CapturePose pose,
    required DateTime takenAt,
    PhotoAlignment? alignment,
  }) async {
    final path = photo.path;
    if (path == null || path.isEmpty) {
      throw const StorageException(StorageFailure.invalidMedia);
    }
    final raw = await _catalog.invokeCatalog<Map<Object?, Object?>>(
      'saveStagedCapture',
      {
        'path': path,
        'journey': journeyId,
        'takenAt': takenAt.toUtc().millisecondsSinceEpoch,
        'pose': pose.name,
        'alignScale': alignment?.scale,
        'alignRadians': alignment?.radians,
        'alignDx': alignment?.translation.dx,
        'alignDy': alignment?.translation.dy,
      },
    );
    if (raw == null) {
      throw const StorageException(StorageFailure.unavailable);
    }
    final saved = parseCapturedPhoto(raw);
    if (photo.sha256 != null && photo.sha256 != saved.sha256) {
      throw const StorageException(StorageFailure.integrity);
    }
    return saved;
  }

  @override
  Future<List<CaptureInput>> pickPhotos() async {
    try {
      final tokens = await _media.invokeListMethod<String>('pickPhotos') ?? [];
      if (tokens.isEmpty) return const [];
      final photos = <CaptureInput>[];
      for (final (index, token) in tokens.indexed) {
        try {
          final staged = await _media.invokeMapMethod<String, Object?>(
            'stagePickedPhoto',
            {'token': token},
          );
          if (staged == null) {
            photos.add(UnavailablePick(index));
          } else {
            photos.add(ProductionCameraDriver.parseStagedNativePhoto(staged));
          }
        } catch (_) {
          photos.add(UnavailablePick(index));
        }
      }
      return photos;
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  @override
  Future<void> discard(NativePhoto photo) async {
    try {
      await _media.invokeMethod<void>('discardStagedPhoto', {
        'ticket': photo.ticket,
      });
    } on MissingPluginException {
      // Ignore on unsupported hosts.
    } on PlatformException {
      // Safe best-effort cleanup.
    }
  }

  @override
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0}) =>
      listCaptures(journeyId: journey, offset: offset);

  @override
  Future<List<CapturedPhoto>> listCaptures({
    String? journeyId,
    CapturePose? pose,
    int offset = 0,
    int limit = 16,
  }) async {
    final raw = await _catalog.invokeCatalog<List<Object?>>('listCaptures', {
      'journey': journeyId,
      'pose': pose?.name,
      'offset': offset,
      'limit': limit,
    });
    if (raw == null) return const [];
    return [
      for (final item in raw)
        if (item is Map<Object?, Object?>) parseCapturedPhoto(item),
    ];
  }

  @override
  Future<Uint8List> archiveThumbnail(String original) async {
    final bytes = await _catalog.invokeCatalog<Uint8List>(
      'readArchiveThumbnail',
      {'id': original},
    );
    if (bytes == null) {
      throw const StorageException(StorageFailure.missing);
    }
    return bytes;
  }

  @override
  Future<Uint8List> read(String id) => readOriginal(id);

  @override
  Future<Uint8List> readOriginal(String id) async {
    final bytes = await _catalog.invokeCatalog<Uint8List>('readMedia', {
      'id': id,
    });
    if (bytes == null) {
      throw const StorageException(StorageFailure.missing);
    }
    return bytes;
  }

  @override
  Future<void> moveToRecentlyDeleted(String id, DateTime removedAt) =>
      _catalog.invokeCatalog<void>('moveToRecentlyDeleted', {
        'id': id,
        'removedAt': removedAt.toUtc().millisecondsSinceEpoch,
      });

  @override
  Future<List<TrashedPhoto>> listRecentlyDeleted({
    String? journeyId,
    required DateTime now,
  }) async {
    final raw = await _catalog.invokeCatalog<List<Object?>>(
      'listRecentlyDeleted',
      {
        'journey': journeyId,
        'nowMs': now.toUtc().millisecondsSinceEpoch,
      },
    );
    if (raw == null) return const [];
    return [
      for (final item in raw)
        if (item is Map<Object?, Object?>)
          TrashedPhoto(
            photo: parseCapturedPhoto(item),
            removedAt: DateTime.fromMillisecondsSinceEpoch(
              (item['removedAt']! as num).toInt(),
              isUtc: true,
            ),
            purgeAt: DateTime.fromMillisecondsSinceEpoch(
              (item['purgeAt']! as num).toInt(),
              isUtc: true,
            ),
            restorable: item['restorable'] == true,
          ),
    ];
  }

  @override
  Future<void> restoreFromRecentlyDeleted(String id, DateTime now) =>
      _catalog.invokeCatalog<void>('restoreFromRecentlyDeleted', {
        'id': id,
        'nowMs': now.toUtc().millisecondsSinceEpoch,
      });

  @override
  Future<void> permanentlyDeletePhoto(String id) =>
      _catalog.invokeCatalog<void>('permanentlyDeletePhoto', {'id': id});

  @override
  Future<int> purgeExpired(DateTime now) async =>
      await _catalog.invokeCatalog<int>('purgeExpiredRecentlyDeleted', {
        'nowMs': now.toUtc().millisecondsSinceEpoch,
      }) ??
      0;

  @override
  Future<void> close() async {
    try {
      await _media.invokeMethod<void>('discardAllStaged');
    } on MissingPluginException {
      // Ignore on unsupported hosts.
    }
  }

  static CapturedPhoto parseCapturedPhoto(Map<Object?, Object?> data) {
    final id = data['id'];
    final sha256 = data['sha256'];
    final byteCount = data['byteCount'];
    final takenAt = data['takenAt'];
    final poseRaw = data['pose'];
    if (id is! String ||
        sha256 is! String ||
        byteCount is! num ||
        takenAt is! num ||
        poseRaw is! String) {
      throw const StorageException(StorageFailure.unavailable);
    }
    final pose = CapturePose.values.asNameMap()[poseRaw];
    if (pose == null) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return CapturedPhoto(
      id: id,
      sha256: sha256,
      byteCount: byteCount.toInt(),
      takenAt: DateTime.fromMillisecondsSinceEpoch(
        takenAt.toInt(),
        isUtc: true,
      ),
      pose: pose,
      orientation: (data['orientation'] as num?)?.toInt() ?? 1,
      journey: data['journey'] as String?,
      exifDate: data['exifDate'] as String?,
      thumbnail: data['thumbnail'] as String?,
      duplicate: data['duplicate'] == true,
    );
  }
}
