import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'features/capture/data/android_capture_library.dart';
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
  runApp(
    CaptureLabApp(
      initialScene: CaptureLabScene.launcher,
      driver: SampleCamera(),
      library: AndroidCaptureLibrary(AndroidPrivateStorageProbe(), (
        environment: StorageEnvironment.syntheticPreview,
        account: 'fixture-phase2e',
      )),
    ),
  );
}
