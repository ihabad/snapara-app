import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'features/showcase/showcase_app.dart';

void main() => runShowcase();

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
