import 'package:flutter/services.dart';

import '../domain/offline_access.dart';
import '../domain/private_storage.dart';

typedef DevicePrivacyState = ({
  bool credentialConfigured,
  bool deviceLocked,
  bool biometricOrCredentialAvailable,
  OfflineClockSample clock,
});

typedef VaultOverviewCounts = ({
  int journeyCount,
  int photoCount,
  int timelineEntryCount,
});

abstract interface class PrivateVaultGateway {
  Future<DevicePrivacyState?> readDevicePrivacyFacts();
  Future<bool> authenticateUser({
    required String account,
    required String title,
    required String subtitle,
  });
  Future<void> saveOfflineGrant({
    required String account,
    required OfflineClockSample sample,
  });
  Future<OfflineClockSample?> readOfflineGrant(String account);
  Future<void> clearOfflineGrant(String account);
  Future<void> open(StorageIdentity identity);
  Future<void> close();
  Future<VaultOverviewCounts> loadWorkspaceOverview();
  Future<StoredMedia> saveOriginal(Uint8List bytes);
  Future<StoredMedia> saveOriginalFile(String path);
  Future<StoredMedia> saveThumbnail(String originalId, Uint8List bytes);
  Future<Uint8List> readMedia(String id);
  Future<void> readOriginalToFile(String id, String destinationPath);
}

abstract interface class PrivateCatalogGateway {
  Future<T?> invokeCatalog<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]);
}

abstract interface class OfflineGrantCleaner {
  Future<void> clearAllOfflineGrants();
}

abstract interface class SecureWindowController {
  Future<void> setSecureWindow(bool secure);
}

final class AndroidPrivateVaultGateway
    implements
        PrivateVaultGateway,
        PrivateStorage,
        PrivateCatalogGateway,
        OfflineGrantCleaner,
        SecureWindowController {
  AndroidPrivateVaultGateway({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('app.snapara/private_vault');

  final MethodChannel _channel;
  void Function(StorageFailure failure)? onSessionInvalidated;
  String? _lease;
  Future<void> _serial = Future.value();

  @override
  Future<DevicePrivacyState?> readDevicePrivacyFacts() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'readDevicePrivacyFacts',
      );
      if (raw == null) return null;
      return (
        credentialConfigured: raw['credentialConfigured'] as bool? ?? false,
        deviceLocked: raw['deviceLocked'] as bool? ?? true,
        biometricOrCredentialAvailable:
            raw['biometricOrCredentialAvailable'] as bool? ?? false,
        clock: _parseClock(raw),
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<bool> authenticateUser({
    required String account,
    required String title,
    required String subtitle,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('authenticateUser', {
        'account': account,
        'title': title,
        'subtitle': subtitle,
      });
      return result == true;
    } on MissingPluginException {
      throw const StorageException(StorageFailure.unavailable);
    } on PlatformException catch (error) {
      throw StorageException(_mapErrorCode(error.code));
    }
  }

  @override
  Future<void> saveOfflineGrant({
    required String account,
    required OfflineClockSample sample,
  }) => _run(() async {
    try {
      await _channel.invokeMethod<void>('saveOfflineGrant', {
        'account': account,
        'bootSession': sample.bootSession,
        'elapsedMs': sample.elapsed.inMilliseconds,
        'wallMs': sample.wallTime.millisecondsSinceEpoch,
      });
    } on MissingPluginException {
      // No-op in headless host environments without Android channel.
    } on PlatformException catch (error) {
      throw StorageException(_mapErrorCode(error.code));
    }
  });

  @override
  Future<OfflineClockSample?> readOfflineGrant(String account) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'readOfflineGrant',
        {'account': account},
      );
      if (raw == null) return null;
      return _parseClock(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> clearOfflineGrant(String account) async {
    try {
      await _channel.invokeMethod<void>('clearOfflineGrant', {
        'account': account,
      });
    } on MissingPluginException {
      // No-op in unit tests without Android channel.
    } on PlatformException {
      // Best-effort clearing during sign-out.
    }
  }

  @override
  Future<void> clearAllOfflineGrants() async {
    try {
      await _channel.invokeMethod<void>('clearAllOfflineGrants');
    } on MissingPluginException {
      // No-op in unit tests without Android channel.
    } on PlatformException {
      // Best-effort clearing during sign-out or account switch.
    }
  }

  @override
  Future<void> setSecureWindow(bool secure) async {
    try {
      await _channel.invokeMethod<void>('setSecureWindow', {'secure': secure});
    } on MissingPluginException {
      // No-op in unit tests without Android channel.
    } on PlatformException {
      // Best-effort secure-window synchronization.
    }
  }

  @override
  Future<void> open(StorageIdentity identity) => _run(() async {
    if (identity.environment != StorageEnvironment.production) {
      throw const StorageException(StorageFailure.locked);
    }
    _lease = null;
    try {
      final lease = await _channel.invokeMethod<String>('open', {
        'account': identity.account,
      });
      if (lease == null || lease.isEmpty) {
        throw const StorageException(StorageFailure.unavailable);
      }
      _lease = lease;
    } on MissingPluginException {
      throw const StorageException(StorageFailure.unavailable);
    } on PlatformException catch (error) {
      throw StorageException(_mapErrorCode(error.code));
    }
  });

  Future<bool> verifyActiveSession() => _run(() async {
    final lease = _lease;
    if (lease == null) return false;
    try {
      final open = await _channel.invokeMethod<bool>('isSessionOpen', {
        'lease': lease,
      });
      if (open == true) return true;
      _lease = null;
      return false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      _lease = null;
      return false;
    }
  });

  @override
  Future<void> close() => _run(() async {
    _lease = null;
    try {
      await _channel.invokeMethod<void>('close');
    } on MissingPluginException {
      // Ignore outside Android runtime.
    } on PlatformException {
      // Native side closes on revoke/pause anyway.
    }
  });

  @override
  Future<T?> invokeCatalog<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) => _run(() => _invokeWithLease<T>(method, arguments));

  @override
  Future<VaultOverviewCounts> loadWorkspaceOverview() => _run(() async {
    final raw = await _invokeWithLease<Map<Object?, Object?>>(
      'loadWorkspaceOverview',
    );
    if (raw == null) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return (
      journeyCount: (raw['journeyCount'] as num?)?.toInt() ?? 0,
      photoCount: (raw['photoCount'] as num?)?.toInt() ?? 0,
      timelineEntryCount: (raw['timelineCount'] as num?)?.toInt() ?? 0,
    );
  });

  @override
  Future<StoredMedia> saveOriginal(Uint8List bytes) => _run(() async {
    final result = await _invokeWithLease<Map<Object?, Object?>>(
      'saveOriginal',
      {'bytes': bytes},
    );
    return _parseStoredMedia(result);
  });

  @override
  Future<StoredMedia> saveOriginalFile(String path) => _run(() async {
    final result = await _invokeWithLease<Map<Object?, Object?>>(
      'saveOriginalFile',
      {'path': path},
    );
    return _parseStoredMedia(result);
  });

  @override
  Future<StoredMedia> saveThumbnail(String originalId, Uint8List bytes) =>
      _run(() async {
        final result = await _invokeWithLease<Map<Object?, Object?>>(
          'saveThumbnail',
          {'parent': originalId, 'bytes': bytes},
        );
        return _parseStoredMedia(result);
      });

  @override
  Future<Uint8List> readMedia(String id) => _run(() async {
    final bytes = await _invokeWithLease<Uint8List>('readMedia', {'id': id});
    if (bytes == null) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return bytes;
  });

  @override
  Future<void> readOriginalToFile(String id, String destinationPath) =>
      _run(() async {
        final ok = await _invokeWithLease<bool>('readOriginalToFile', {
          'id': id,
          'destinationPath': destinationPath,
        });
        if (ok != true) {
          throw const StorageException(StorageFailure.unavailable);
        }
      });

  Future<T?> _invokeWithLease<T>(
    String method, [
    Map<String, Object?> arguments = const {},
  ]) async {
    final lease = _lease;
    if (lease == null) {
      throw const StorageException(StorageFailure.locked);
    }
    try {
      final result = await _channel.invokeMethod<T>(method, {
        ...arguments,
        'lease': lease,
      });
      if (method == 'restoreEncryptedBackup' &&
          result is Map &&
          result['lease'] is String) {
        _lease = result['lease'] as String;
      } else if (method == 'eraseLocalVault') {
        _lease = null;
        onSessionInvalidated?.call(StorageFailure.locked);
      }
      return result;
    } on MissingPluginException {
      throw const StorageException(StorageFailure.unavailable);
    } on PlatformException catch (error) {
      final failure = _mapErrorCode(error.code);
      if (failure == StorageFailure.locked ||
          failure == StorageFailure.integrity ||
          failure == StorageFailure.recovery) {
        _lease = null;
        onSessionInvalidated?.call(failure);
      }
      throw StorageException(failure);
    }
  }

  Future<T> _run<T>(Future<T> Function() action) {
    final next = _serial.then((_) => action());
    _serial = next.then((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  static StoredMedia _parseStoredMedia(Map<Object?, Object?>? raw) {
    if (raw == null) {
      throw const StorageException(StorageFailure.unavailable);
    }
    final id = raw['id'];
    final sha256 = raw['sha256'];
    final byteCount = raw['byteCount'];
    if (id is! String || sha256 is! String || byteCount is! num) {
      throw const StorageException(StorageFailure.unavailable);
    }
    return StoredMedia(id: id, sha256: sha256, byteCount: byteCount.toInt());
  }

  static OfflineClockSample _parseClock(Map<String, dynamic> raw) => (
    bootSession: (raw['bootSession'] as num?)?.toInt() ?? -1,
    elapsed: Duration(milliseconds: (raw['elapsedMs'] as num?)?.toInt() ?? -1),
    wallTime: DateTime.fromMillisecondsSinceEpoch(
      (raw['wallMs'] as num?)?.toInt() ?? 0,
      isUtc: true,
    ),
  );

  static StorageFailure _mapErrorCode(String code) {
    if (code == 'credentialRequired') return StorageFailure.locked;
    return StorageFailure.values.firstWhere(
      (candidate) => candidate.name == code,
      orElse: () => StorageFailure.unavailable,
    );
  }
}
