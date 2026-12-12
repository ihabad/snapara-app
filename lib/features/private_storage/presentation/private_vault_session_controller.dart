import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/android_private_vault.dart';
import '../domain/device_presence.dart';
import '../domain/offline_access.dart';
import '../domain/private_storage.dart';

final class OfflineAccessExpiredException implements Exception {
  const OfflineAccessExpiredException(this.decision);

  final OfflineAccessDecision decision;
}

/// Coordinates Android foreground presence, Keyguard/BiometricPrompt unlock,
/// and 7-day monotonic offline grants before opening any production vault.
final class PrivateVaultSessionController extends ChangeNotifier
    with WidgetsBindingObserver {
  PrivateVaultSessionController(
    this._gateway, {
    this.observeAppLifecycle = true,
  }) {
    if (_gateway case final AndroidPrivateVaultGateway androidGateway) {
      androidGateway.onSessionInvalidated = handleGatewaySessionInvalidated;
    }
    if (observeAppLifecycle) {
      WidgetsBinding.instance.addObserver(this);
      _visibility = _mapLifecycle(WidgetsBinding.instance.lifecycleState);
      _presence.setVisibility(_visibility);
    } else {
      _visibility = PrivateAppVisibility.foreground;
      _presence.setVisibility(_visibility);
    }
  }

  void handleGatewaySessionInvalidated(StorageFailure failure) {
    if (_disposed) return;
    _generation++;
    if (failure == StorageFailure.locked) {
      _presence.revoke();
    }
    if (_vaultOpen) {
      _vaultOpen = false;
    }
    notifyListeners();
  }

  final PrivateVaultGateway _gateway;
  final bool observeAppLifecycle;
  final DevicePresence _presence = DevicePresence();
  final OfflineGrantSession _grants = OfflineGrantSession();

  StorageIdentity? _identity;
  Completer<void>? _foregroundWaiter;
  int _generation = 0;
  bool _disposed = false;
  bool _vaultOpen = false;
  bool _sawInactiveWhileOpen = false;
  bool _userCanceledLastPrompt = false;
  PrivateAppVisibility _visibility = PrivateAppVisibility.background;
  OfflineAccessDecision _lastOfflineDecision =
      OfflineAccessDecision.missingGrant;

  StorageIdentity? get activeIdentity => _identity;
  bool get isVaultOpen => _vaultOpen;
  bool get isForeground => _visibility == PrivateAppVisibility.foreground;
  bool get hasPresenceLease =>
      _identity != null && _presence.permits(_identity!);
  bool get userCanceledLastPrompt => _userCanceledLastPrompt;
  OfflineAccessDecision get lastOfflineDecision => _lastOfflineDecision;
  OfflineGrant? get currentGrant => _grants.grant;

  static StorageIdentity productionIdentity(String uid) => (
    environment: StorageEnvironment.production,
    account: uid,
  );

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    final visibility = _mapLifecycle(state);
    _visibility = visibility;
    _presence.setVisibility(visibility);
    if (visibility == PrivateAppVisibility.foreground) {
      final waiter = _foregroundWaiter;
      if (waiter != null && !waiter.isCompleted) {
        waiter.complete();
      }
      _foregroundWaiter = null;
      if (_vaultOpen && _sawInactiveWhileOpen) {
        _sawInactiveWhileOpen = false;
        unawaited(_reconcileSessionAfterInactive(_generation));
      } else {
        _sawInactiveWhileOpen = false;
      }
      notifyListeners();
      return;
    }
    if (visibility == PrivateAppVisibility.inactive && _vaultOpen) {
      _sawInactiveWhileOpen = true;
      return;
    }
    if (visibility == PrivateAppVisibility.background) {
      _generation++;
      _sawInactiveWhileOpen = false;
      _userCanceledLastPrompt = false;
      if (_vaultOpen) {
        _vaultOpen = false;
        unawaited(_gateway.close());
      }
      final waiter = _foregroundWaiter;
      if (waiter != null && !waiter.isCompleted) {
        waiter.complete();
      }
      _foregroundWaiter = null;
      notifyListeners();
    }
  }

  Future<void> syncAccount(
    String? uid, {
    required bool onlineVerified,
    bool explicitlySignedOut = false,
  }) async {
    if (_disposed) return;
    final previous = _identity;
    final next = uid == null ? null : productionIdentity(uid);
    if (previous != next) {
      _generation++;
      _sawInactiveWhileOpen = false;
      _userCanceledLastPrompt = false;
      _presence.selectAccount(next);
      _grants.selectAccount(next);
      _identity = next;
      if (_vaultOpen) {
        _vaultOpen = false;
        await _gateway.close();
      }
      if (previous != null && (explicitlySignedOut || next != null)) {
        await _gateway.clearOfflineGrant(previous.account);
        if (_gateway case final OfflineGrantCleaner cleaner) {
          await cleaner.clearAllOfflineGrants();
        }
      }
      if (next != null && !onlineVerified) {
        await _restoreGrantFromDevice(next);
      }
    }

    if (uid != null && next != null && onlineVerified) {
      await recordOnlineVerification(uid);
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> revokeAndClearAccount(String? uid) async {
    _generation++;
    _vaultOpen = false;
    _userCanceledLastPrompt = false;
    _identity = null;
    _presence.selectAccount(null);
    _grants.selectAccount(null);
    await _gateway.close();
    if (uid != null) {
      await _gateway.clearOfflineGrant(uid);
    }
    if (_gateway case final OfflineGrantCleaner cleaner) {
      await cleaner.clearAllOfflineGrants();
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> clearAllOfflineGrantsOnSignOut() async {
    if (_gateway case final OfflineGrantCleaner cleaner) {
      await cleaner.clearAllOfflineGrants();
    }
  }

  Future<void> setSecureWindow(bool secure) async {
    if (_gateway case final SecureWindowController controller) {
      await controller.setSecureWindow(secure);
    }
  }

  Future<void> recordOnlineVerification(String uid) async {
    final identity = productionIdentity(uid);
    if (_identity != identity) {
      _identity = identity;
      _presence.selectAccount(identity);
      _grants.selectAccount(identity);
    }
    final attempt = _grants.beginVerification();
    if (attempt == null) return;
    final facts = await _gateway.readDevicePrivacyFacts();
    if (_disposed || _identity != identity) return;
    if (facts == null) {
      _grants.finishVerification(
        attempt,
        outcome: AccountVerificationOutcome.cachedOnly,
      );
      return;
    }
    _grants.finishVerification(
      attempt,
      outcome: AccountVerificationOutcome.authoritativeVerified,
      clock: facts.clock,
    );
    if (_grants.grant != null) {
      await _gateway.saveOfflineGrant(
        account: uid,
        sample: _grants.grant!.verifiedAt,
      );
      _lastOfflineDecision = OfflineAccessDecision.allowed;
    }
  }

  Future<OfflineAccessDecision> evaluateOfflineEligibility(String uid) async {
    final identity = productionIdentity(uid);
    if (_identity != identity) {
      await syncAccount(uid, onlineVerified: false);
    }
    if (_grants.grant == null) {
      await _restoreGrantFromDevice(identity);
    }
    final facts = await _gateway.readDevicePrivacyFacts();
    final decision = OfflineAccessPolicy.evaluateGrantEligibility(
      account: identity,
      grant: _grants.grant,
      now: facts?.clock,
    );
    _lastOfflineDecision = decision;
    return decision;
  }

  Future<bool> hasValidOfflineGrant(String uid) async {
    final decision = await evaluateOfflineEligibility(uid);
    return decision == OfflineAccessDecision.allowed;
  }

  Future<VaultOverviewCounts> openAndLoadOverview({
    required String uid,
    required bool isOnlineVerified,
    required bool interactiveUnlock,
    required String promptTitle,
    required String promptSubtitle,
    bool requireBiometricUnlock = true,
  }) async {
    final identity = productionIdentity(uid);
    if (_identity != identity) {
      await syncAccount(uid, onlineVerified: isOnlineVerified);
    }
    final generation = _generation;

    if (!isOnlineVerified) {
      final decision = await evaluateOfflineEligibility(uid);
      if (_disposed || generation != _generation || _identity != identity) {
        throw const StorageException(StorageFailure.locked);
      }
      if (decision != OfflineAccessDecision.allowed) {
        throw OfflineAccessExpiredException(decision);
      }
    }

    final facts = await _gateway.readDevicePrivacyFacts();
    if (_disposed || generation != _generation || _identity != identity) {
      throw const StorageException(StorageFailure.locked);
    }

    if (requireBiometricUnlock) {
      if (facts == null) {
        _presence.updateSecurity(DeviceSecurity.unavailable);
        throw const StorageException(StorageFailure.unavailable);
      }
      if (!facts.credentialConfigured) {
        _presence.updateSecurity(DeviceSecurity.credentialRequired);
        throw const StorageException(StorageFailure.locked);
      }
      if (facts.deviceLocked) {
        _presence.updateSecurity(DeviceSecurity.locked);
        throw const StorageException(StorageFailure.locked);
      }
      _presence.updateSecurity(DeviceSecurity.ready);

      if (!_presence.permits(identity)) {
        if (!interactiveUnlock && _userCanceledLastPrompt) {
          throw const StorageException(StorageFailure.locked);
        }
        final request = _presence.begin();
        if (request == null) {
          throw const StorageException(StorageFailure.locked);
        }
        final authenticated = await _gateway.authenticateUser(
          account: uid,
          title: promptTitle,
          subtitle: promptSubtitle,
        );
        if (_disposed || generation != _generation || _identity != identity) {
          _presence.revoke();
          throw const StorageException(StorageFailure.locked);
        }
        _presence.complete(request, authenticated: authenticated);
        if (!authenticated) {
          _userCanceledLastPrompt = true;
          throw const StorageException(StorageFailure.locked);
        }
        _userCanceledLastPrompt = false;
        if (!_presence.permits(identity) && observeAppLifecycle) {
          await _waitForForegroundResume();
        }
        if (_disposed ||
            generation != _generation ||
            _identity != identity ||
            !_presence.permits(identity)) {
          throw const StorageException(StorageFailure.locked);
        }
      }
    } else {
      if (observeAppLifecycle) {
        if (_visibility == PrivateAppVisibility.inactive) {
          await _waitForForegroundResume();
        }
        if (_disposed || generation != _generation || _identity != identity) {
          throw const StorageException(StorageFailure.locked);
        }
        if (_visibility == PrivateAppVisibility.background) {
          throw const StorageException(StorageFailure.locked);
        }
      }
      if (facts != null) {
        _presence.updateSecurity(
          facts.deviceLocked
              ? DeviceSecurity.locked
              : (facts.credentialConfigured
                  ? DeviceSecurity.ready
                  : DeviceSecurity.credentialRequired),
        );
      }
      _userCanceledLastPrompt = false;
    }

    if (!_vaultOpen) {
      var opened = false;
      for (final delayMs in const [80, 180]) {
        try {
          await _gateway.open(identity);
          opened = true;
          break;
        } on StorageException catch (error) {
          if (!requireBiometricUnlock &&
              error.failure == StorageFailure.locked &&
              observeAppLifecycle &&
              isForeground &&
              !_disposed &&
              generation == _generation &&
              _identity == identity) {
            // Allow Android ActivityLifecycleCallbacks.onActivityResumed settle windows.
            await Future<void>.delayed(Duration(milliseconds: delayMs));
            if (_disposed ||
                generation != _generation ||
                _identity != identity ||
                !isForeground) {
              throw const StorageException(StorageFailure.locked);
            }
          } else {
            rethrow;
          }
        }
      }
      if (!opened) {
        await _gateway.open(identity);
      }
      if (_disposed || generation != _generation || _identity != identity) {
        await _gateway.close();
        throw const StorageException(StorageFailure.locked);
      }
      _vaultOpen = true;
    }

    final overview = await _gateway.loadWorkspaceOverview();
    if (_disposed || generation != _generation || _identity != identity) {
      throw const StorageException(StorageFailure.locked);
    }
    return overview;
  }

  Future<void> _restoreGrantFromDevice(StorageIdentity identity) async {
    final stored = await _gateway.readOfflineGrant(identity.account);
    if (stored == null || _disposed || _identity != identity) return;
    try {
      _grants.restoreVerifiedGrant(
        OfflineGrant.restored(identity: identity, verifiedAt: stored),
      );
    } on ArgumentError {
      // Ignore corrupt/unusable stored sample and require online check.
    }
  }

  Future<void> _waitForForegroundResume() async {
    if (_mapLifecycle(WidgetsBinding.instance.lifecycleState) ==
        PrivateAppVisibility.foreground) {
      _presence.setVisibility(PrivateAppVisibility.foreground);
      return;
    }
    final waiter = Completer<void>();
    _foregroundWaiter = waiter;
    try {
      await waiter.future.timeout(const Duration(seconds: 2));
    } on TimeoutException {
      // Let caller evaluate _presence.permits(identity) and fail closed.
    } finally {
      if (identical(_foregroundWaiter, waiter)) {
        _foregroundWaiter = null;
      }
    }
  }

  Future<void> _reconcileSessionAfterInactive(int generation) async {
    final gateway = _gateway;
    if (gateway is! AndroidPrivateVaultGateway) return;
    final stillActive = await gateway.verifyActiveSession();
    if (_disposed || generation != _generation || !_vaultOpen) return;
    if (!stillActive) {
      handleGatewaySessionInvalidated(StorageFailure.locked);
    }
  }

  static PrivateAppVisibility _mapLifecycle(AppLifecycleState? state) =>
      switch (state) {
        AppLifecycleState.resumed => PrivateAppVisibility.foreground,
        AppLifecycleState.inactive => PrivateAppVisibility.inactive,
        AppLifecycleState.hidden ||
        AppLifecycleState.paused ||
        AppLifecycleState.detached ||
        null => PrivateAppVisibility.background,
      };

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    if (_gateway case final AndroidPrivateVaultGateway androidGateway) {
      if (identical(androidGateway.onSessionInvalidated, handleGatewaySessionInvalidated)) {
        androidGateway.onSessionInvalidated = null;
      }
    }
    if (observeAppLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _foregroundWaiter?.complete();
    _foregroundWaiter = null;
    if (_vaultOpen) {
      _vaultOpen = false;
      unawaited(_gateway.close());
    }
    super.dispose();
  }
}
