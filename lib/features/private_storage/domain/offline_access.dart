import 'device_presence.dart';
import 'private_storage.dart';

typedef OfflineClockSample = ({
  int bootSession,
  Duration elapsed,
  DateTime wallTime,
});

enum AccountVerificationOutcome {
  authoritativeVerified,
  authoritativeDenied,
  cachedOnly,
  unavailable,
}

enum OfflineAccessDecision {
  allowed,
  missingGrant,
  wrongAccount,
  deviceLocked,
  unverifiableTime,
  expired,
}

/// The persisted form must come from an integrity-protected per-device store.
/// The policy module does not persist grants or touch Firebase.
final class OfflineGrant {
  const OfflineGrant._(this.identity, this.verifiedAt);

  /// Restores a grant that was loaded from an integrity-protected native store.
  factory OfflineGrant.restored({
    required StorageIdentity identity,
    required OfflineClockSample verifiedAt,
  }) {
    if (!OfflineAccessPolicy._isUsable(verifiedAt)) {
      throw ArgumentError('Invalid offline verification clock sample.');
    }
    return OfflineGrant._(identity, verifiedAt);
  }

  final StorageIdentity identity;
  final OfflineClockSample verifiedAt;
}

abstract final class OfflineAccessPolicy {
  static const maximumAge = Duration(days: 7);
  // Wall time is only a consistency check. Monotonic time controls expiry.
  static const _clockTolerance = Duration(seconds: 2);

  static OfflineGrant? _afterVerification({
    required StorageIdentity currentAccount,
    required StorageIdentity checkedAccount,
    required AccountVerificationOutcome outcome,
    required OfflineGrant? previous,
    required OfflineClockSample? sampledAtVerification,
  }) {
    final currentGrant = previous?.identity == currentAccount ? previous : null;
    if (currentAccount != checkedAccount) return currentGrant;
    return switch (outcome) {
      AccountVerificationOutcome.authoritativeVerified =>
        _isUsable(sampledAtVerification)
            ? OfflineGrant._(currentAccount, sampledAtVerification!)
            : null,
      AccountVerificationOutcome.authoritativeDenied => null,
      AccountVerificationOutcome.cachedOnly ||
      AccountVerificationOutcome.unavailable => currentGrant,
    };
  }

  static OfflineAccessDecision evaluate({
    required StorageIdentity account,
    required OfflineGrant? grant,
    required OfflineClockSample? now,
    required DevicePresence presence,
  }) {
    final grantDecision = evaluateGrantEligibility(
      account: account,
      grant: grant,
      now: now,
    );
    if (grantDecision != OfflineAccessDecision.allowed) {
      if (grantDecision == OfflineAccessDecision.missingGrant ||
          grantDecision == OfflineAccessDecision.wrongAccount) {
        return grantDecision;
      }
      if (!presence.permits(account)) return OfflineAccessDecision.deviceLocked;
      return grantDecision;
    }
    if (!presence.permits(account)) return OfflineAccessDecision.deviceLocked;
    return OfflineAccessDecision.allowed;
  }

  /// Evaluates grant authenticity and 7-day monotonic expiry independently of
  /// foreground biometric lease state so UI can prompt biometric unlock rather
  /// than demanding online re-authentication when only presence is missing.
  static OfflineAccessDecision evaluateGrantEligibility({
    required StorageIdentity account,
    required OfflineGrant? grant,
    required OfflineClockSample? now,
  }) {
    if (grant == null) return OfflineAccessDecision.missingGrant;
    if (account != grant.identity) return OfflineAccessDecision.wrongAccount;
    if (now == null ||
        !_isUsable(now) ||
        now.bootSession != grant.verifiedAt.bootSession) {
      return OfflineAccessDecision.unverifiableTime;
    }
    final elapsed = now.elapsed - grant.verifiedAt.elapsed;
    final wall = now.wallTime.difference(grant.verifiedAt.wallTime);
    if (elapsed.isNegative ||
        wall.isNegative ||
        (wall - elapsed).abs() > _clockTolerance) {
      return OfflineAccessDecision.unverifiableTime;
    }
    if (elapsed >= maximumAge || wall >= maximumAge) {
      return OfflineAccessDecision.expired;
    }
    return OfflineAccessDecision.allowed;
  }

  static bool _isUsable(OfflineClockSample? sample) =>
      sample != null && sample.bootSession >= 0 && !sample.elapsed.isNegative;
}

final class OnlineVerificationAttempt {
  OnlineVerificationAttempt._(this.account);

  final StorageIdentity account;
}

/// Accepts one current authoritative result. Account changes cancel attempts
/// and clear in-memory access. Production persistence must also revoke old grants.
final class OfflineGrantSession {
  StorageIdentity? _account;
  OnlineVerificationAttempt? _attempt;
  OfflineGrant? _grant;

  OfflineGrant? get grant => _grant;

  void selectAccount(StorageIdentity? account) {
    if (_account == account) return;
    _account = account;
    revoke();
  }

  OnlineVerificationAttempt? beginVerification() {
    final account = _account;
    return _attempt = account == null
        ? null
        : OnlineVerificationAttempt._(account);
  }

  void finishVerification(
    OnlineVerificationAttempt attempt, {
    required AccountVerificationOutcome outcome,
    OfflineClockSample? clock,
  }) {
    final account = _account;
    if (!identical(_attempt, attempt) || account == null) return;
    _attempt = null;
    _grant = OfflineAccessPolicy._afterVerification(
      currentAccount: account,
      checkedAccount: attempt.account,
      outcome: outcome,
      previous: _grant,
      sampledAtVerification: clock,
    );
  }

  void restoreVerifiedGrant(OfflineGrant grant) {
    if (_account != grant.identity) return;
    _attempt = null;
    _grant = grant;
  }

  void revoke() {
    _attempt = null;
    _grant = null;
  }
}
