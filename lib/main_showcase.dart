import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'features/premium_showcase/presentation/snapara_showcase_shell.dart';
import 'features/showcase/showcase_app.dart';

/// Debug-only standalone entrypoint for inspecting all 6 Snapara premium
/// showcase screens at real device/emulator DPI without modifying main.dart
/// or app_router.dart.
void main() {
  runApp(const _SnaparaShowcasePreviewApp());
}

@visibleForTesting
void runShowcase({bool reviewCapture = false}) {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kDebugMode ||
      defaultTargetPlatform != TargetPlatform.android ||
      appFlavor != 'local') {
    throw StateError('The showcase requires the local Android debug variant.');
  }
  runApp(
    ShowcaseApp(key: ValueKey(reviewCapture), reviewCapture: reviewCapture),
  );
}

class _SnaparaShowcasePreviewApp extends StatelessWidget {
  const _SnaparaShowcasePreviewApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Snapara Showcase Preview',
      theme: ThemeData.dark(useMaterial3: true),
      home: const SnaparaShowcaseShell(),
    );
  }
}
