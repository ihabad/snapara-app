import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

typedef AppCheckActivator =
    Future<void> Function({required bool debugMode});

@immutable
final class AppCheckActivationStatus {
  const AppCheckActivationStatus({
    required this.activated,
    required this.debugMode,
    required this.timestamp,
    this.failureCode,
    this.failureMessage,
  });

  final bool activated;
  final bool debugMode;
  final DateTime timestamp;
  final String? failureCode;
  final String? failureMessage;
}

/// Best-effort App Check bootstrap with structured diagnostic status.
/// Uses AndroidDebugProvider / AppleDebugProvider in debug builds and
/// Play Integrity / App Attest in profile/release builds.
final class AppCheckBootstrap {
  AppCheckBootstrap._();

  static AppCheckActivationStatus? _lastStatus;
  static AppCheckActivationStatus? get lastStatus => _lastStatus;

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
      _lastStatus = AppCheckActivationStatus(
        activated: true,
        debugMode: isDebug,
        timestamp: DateTime.now().toUtc(),
      );
      return true;
    } catch (error) {
      final code = error is FirebaseException
          ? error.code
          : error.runtimeType.toString();
      final message = error is FirebaseException
          ? (error.message ?? error.toString())
          : error.toString();
      _lastStatus = AppCheckActivationStatus(
        activated: false,
        debugMode: isDebug,
        timestamp: DateTime.now().toUtc(),
        failureCode: code,
        failureMessage: message,
      );
      debugPrint(
        '[AppCheckBootstrap] activation failed '
        '(debugMode=$isDebug, code=$code): $message',
      );
      return false;
    }
  }
}
