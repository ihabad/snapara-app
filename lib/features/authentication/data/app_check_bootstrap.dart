import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

typedef AppCheckActivator =
    Future<void> Function({required bool debugMode});

/// Best-effort App Check bootstrap.
/// Uses AndroidDebugProvider / AppleDebugProvider in debug builds and
/// Play Integrity / App Attest in profile/release builds.
final class AppCheckBootstrap {
  AppCheckBootstrap._();

  static Future<bool> activate({
    FirebaseApp? app,
    bool isDebug = kDebugMode,
    AppCheckActivator? activator,
  }) async {
    try {
      final run =
          activator ??
          ({required bool debugMode}) {
            final instance = app == null
                ? FirebaseAppCheck.instance
                : FirebaseAppCheck.instanceFor(app: app);
            return instance.activate(
              providerAndroid: debugMode
                  ? const AndroidDebugProvider()
                  : const AndroidPlayIntegrityProvider(),
              providerApple: debugMode
                  ? const AppleDebugProvider()
                  : const AppleAppAttestWithDeviceCheckFallbackProvider(),
            );
          };
      await run(debugMode: isDebug);
      return true;
    } catch (_) {
      return false;
    }
  }
}
