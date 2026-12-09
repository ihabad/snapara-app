import 'private_storage.dart';

enum DeviceSecurity { ready, credentialRequired, locked, unavailable }

enum PrivateAppVisibility { foreground, inactive, background }

final class DeviceAuthenticationRequest {
  DeviceAuthenticationRequest._(this.identity);

  final StorageIdentity identity;
}

/// Holds foreground access for one account. The caller supplies native security
/// state and completes only requests delivered by the platform authenticator.
final class DevicePresence {
  StorageIdentity? _identity;
  DeviceSecurity _security = DeviceSecurity.unavailable;
  PrivateAppVisibility _visibility = PrivateAppVisibility.background;
  DeviceAuthenticationRequest? _request;
  bool _authenticatedDuringPrompt = false;
  Object? _lease;

  bool permits(StorageIdentity identity) => leaseFor(identity) != null;

  Object? leaseFor(StorageIdentity identity) =>
      identity == _identity &&
          _visibility == PrivateAppVisibility.foreground &&
          _security == DeviceSecurity.ready
      ? _lease
      : null;

  void selectAccount(StorageIdentity? identity) {
    if (_identity == identity) return;
    _identity = identity;
    revoke();
  }

  void updateSecurity(DeviceSecurity security) {
    if (_security == security) return;
    _security = security;
    revoke();
  }

  void setVisibility(PrivateAppVisibility visibility) {
    _visibility = visibility;
    if (visibility == PrivateAppVisibility.background) {
      revoke();
    } else if (visibility == PrivateAppVisibility.inactive) {
      // A native prompt may temporarily make the app inactive.
      _lease = null;
    } else if (_authenticatedDuringPrompt &&
        _security == DeviceSecurity.ready) {
      _request = null;
      _authenticatedDuringPrompt = false;
      _lease = Object();
    }
  }

  DeviceAuthenticationRequest? begin() {
    final identity = _identity;
    if (identity == null ||
        _request != null ||
        _lease != null ||
        _security != DeviceSecurity.ready ||
        _visibility != PrivateAppVisibility.foreground) {
      return null;
    }
    return _request = DeviceAuthenticationRequest._(identity);
  }

  void complete(
    DeviceAuthenticationRequest request, {
    required bool authenticated,
  }) {
    if (!identical(_request, request) || _authenticatedDuringPrompt) return;
    if (!authenticated) {
      revoke();
      return;
    }
    if (_visibility == PrivateAppVisibility.inactive) {
      _authenticatedDuringPrompt = true;
      return;
    }
    _request = null;
    _lease = _visibility == PrivateAppVisibility.foreground ? Object() : null;
  }

  /// Invalidates the lease and pending prompt after logout, account change or
  /// a native credential or biometric-enrollment change.
  void revoke() {
    _request = null;
    _authenticatedDuringPrompt = false;
    _lease = null;
  }
}
