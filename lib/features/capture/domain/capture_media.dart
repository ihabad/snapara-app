import 'dart:typed_data';

enum CapturePose { front, left, right, back }

enum SmartCameraMode {
  fullBody,
  mirrorSelfie,
  handsFree,
  foodScanner,
  galleryImport,
}

enum CameraFacing { front, rear }

enum CameraAccess { permission, denied, blocked, unavailable, ready }

sealed class CaptureInput {
  const CaptureInput();
}

enum SamplePhoto implements CaptureInput {
  first(1, 'assets/showcase/fixture-1.jpg'),
  second(2, 'assets/showcase/fixture-2.jpg');

  const SamplePhoto(this.slot, this.asset);
  final int slot;
  final String asset;
}

final class NativePhoto extends CaptureInput {
  const NativePhoto({
    required this.ticket,
    required this.preview,
    required this.width,
    required this.height,
    this.sha256,
    this.path,
    this.exifDate,
    this.suggestedTakenAt,
    this.orientation,
  });

  final String ticket;
  final Uint8List preview;
  final int width;
  final int height;
  final String? sha256;
  final String? path;
  final String? exifDate;
  final DateTime? suggestedTakenAt;
  final int? orientation;
}

/// A picker item that could not be admitted into the synthetic fixture scope.
final class UnavailablePick extends CaptureInput {
  const UnavailablePick(this.index);

  final int index;
}

typedef CaptureTexture = ({
  int id,
  int width,
  int height,
  int quarterTurns,
  bool mirror,
});

abstract interface class CaptureDriver {
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  });
  Future<CaptureInput> capture(CameraFacing facing);
  Future<void> close();
}

abstract interface class DeviceCaptureDriver implements CaptureDriver {
  CaptureTexture? get texture;
  Stream<void> get interruptions;
  Future<void> openSettings();
}

/// The debug driver has no permission or device camera APIs.
final class SampleCamera implements CaptureDriver {
  SampleCamera({
    this.initial = CameraAccess.permission,
    this.requested = CameraAccess.ready,
  });

  final CameraAccess initial;
  final CameraAccess requested;
  bool _allowed = false;

  @override
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  }) async {
    if (requestAccess) _allowed = requested == CameraAccess.ready;
    return _allowed
        ? CameraAccess.ready
        : (requestAccess ? requested : initial);
  }

  @override
  Future<SamplePhoto> capture(CameraFacing facing) async =>
      facing == CameraFacing.front ? SamplePhoto.first : SamplePhoto.second;

  @override
  Future<void> close() async {}
}

typedef CaptureRequest = ({
  CaptureInput photo,
  String journey,
  CapturePose pose,
  DateTime takenAt,
});

final class CapturedPhoto {
  const CapturedPhoto({
    required this.id,
    required this.sha256,
    required this.byteCount,
    required this.takenAt,
    required this.pose,
    required this.orientation,
    this.journey,
    this.exifDate,
    this.thumbnail,
    this.duplicate = false,
  });

  final String id;
  final String sha256;
  final int byteCount;
  final DateTime takenAt;
  final CapturePose pose;
  final int orientation;
  final String? journey;
  final String? exifDate;
  final String? thumbnail;
  final bool duplicate;
}

abstract interface class CaptureLibrary {
  Future<CapturedPhoto> saveSample(CaptureRequest request);
  Future<List<CapturedPhoto>> list(String? journey, {int offset = 0});
  Future<Uint8List> read(String id);
  Future<void> close();
}

abstract interface class NativeMediaLibrary implements CaptureLibrary {
  Future<List<CaptureInput>> pickPhotos();
  Future<void> discard(NativePhoto photo);
  Future<Uint8List> archiveThumbnail(String original);
}
