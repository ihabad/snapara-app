import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'features/capture/data/android_capture_library.dart';
import 'features/capture/data/android_camera_driver.dart';
import 'features/capture/domain/capture_media.dart';
import 'features/capture/presentation/capture_lab.dart';
import 'features/private_storage/data/android_private_storage_probe.dart';
import 'features/private_storage/domain/private_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode ||
      defaultTargetPlatform != TargetPlatform.android ||
      appFlavor != 'local') {
    throw StateError(
      'The capture lab is available only in the Android local debug build.',
    );
  }
  const native = bool.fromEnvironment('SNAPARA_NATIVE_MEDIA');
  final library = AndroidCaptureLibrary(AndroidPrivateStorageProbe(), (
    environment: StorageEnvironment.syntheticPreview,
    account: native ? 'fixture-phase2f' : 'fixture-phase2e',
  ));
  runApp(
    CaptureLabApp(
      initialScene: CaptureLabScene.launcher,
      driver: native ? AndroidCameraDriver(library) : SampleCamera(),
      library: library,
      nativePicker: native,
      journey: native ? 'fixture-native-media' : 'fixture-phase2e',
    ),
  );
}
