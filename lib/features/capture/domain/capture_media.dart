import 'dart:typed_data';

enum CapturePose { front, left, right, back }

enum CameraFacing { front, rear }

enum CameraAccess { permission, denied, blocked, unavailable, ready }

enum SamplePhoto {
  first(1, 'assets/showcase/fixture-1.jpg'),
  second(2, 'assets/showcase/fixture-2.jpg');

  const SamplePhoto(this.slot, this.asset);
  final int slot;
  final String asset;
}

abstract interface class CaptureDriver {
  Future<CameraAccess> initialize(
    CameraFacing facing, {
    required bool requestAccess,
  });
  Future<SamplePhoto> capture(CameraFacing facing);
  Future<void> close();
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
  SamplePhoto photo,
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
