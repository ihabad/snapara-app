import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [arguments]) async {
    final prefix = name.startsWith('native-') ? '' : 'synthetic-';
    final image = File('docs/phase-2f/screenshots/$prefix$name.png');
    await image.parent.create(recursive: true);
    await image.writeAsBytes(bytes, flush: true);
    return true;
  },
);
