import 'package:flutter/services.dart';

import '../domain/device_presence.dart';
import '../domain/offline_access.dart';
import '../domain/private_storage.dart';

typedef DevicePrivacyFacts = ({
  DeviceSecurity security,
  OfflineClockSample? clock,
});

/// Probe-only input provider. Native readiness is distinct from a successful
/// authentication challenge. No production route uses this adapter.
final class AndroidPrivacyProbe {
  const AndroidPrivacyProbe([
    this._channel = const MethodChannel('app.snapara/private_storage_probe'),
  ]);

  final MethodChannel _channel;

  Future<DevicePrivacyFacts> read() async {
    try {
      final response = await _channel.invokeMapMethod<String, Object>(
        'readSyntheticPrivacyFacts',
      );
      if (response case {
        'credentialConfigured': final bool configured,
        'deviceLocked': final bool locked,
        'bootSession': final int boot,
        'elapsedMs': final int elapsed,
        'wallMs': final int wall,
      }) {
        return (
          security: !configured
              ? DeviceSecurity.credentialRequired
              : locked
              ? DeviceSecurity.locked
              : DeviceSecurity.ready,
          clock: boot < 0 || elapsed < 0
              ? null
              : (
                  bootSession: boot,
                  elapsed: Duration(milliseconds: elapsed),
                  wallTime: DateTime.fromMillisecondsSinceEpoch(
                    wall,
                    isUtc: true,
                  ),
                ),
        );
      }
    } on MissingPluginException {
      // Only the opted-in host provides these OS facts.
    } on PlatformException {
      // Unavailable facts fail closed.
    }
    throw const StorageException(StorageFailure.unavailable);
  }
}
